"""把 Godot Web 匯出結果打包成可上傳到「單檔 ≤ 32 MiB、只收特定副檔名」的靜態託管。

用法：
    godot --headless --path . --export-release "Web" build/web/index.html
    python3 tools/package_web.py build/web dist/web

處理：
  - index.wasm (≈38 MB) 拆成 index.part1.wasm / index.part2.wasm
  - index.pck 轉成 base64 的 index.pck.txt
  - 在 index.html 注入 fetch 攔截器，瀏覽器端還原
一般網站 (itch.io、GitHub Pages) 不需要這步，直接上傳 build/web 即可。
"""
import base64, os, shutil, sys

LOADER = """<script>
// 單檔上限 32 MiB：wasm 拆兩段在瀏覽器端接回；.pck 以 base64 .txt 傳輸後解碼。
(function () {
	const origFetch = window.fetch.bind(window);
	const parts = ['index.part1.wasm', 'index.part2.wasm'];
	window.fetch = function (input, init) {
		const url = typeof input === 'string' ? input : (input && input.url) || '';
		if (/(^|\\/)index\\.pck(\\?|$)/.test(url)) {
			return origFetch('index.pck.txt').then((r) => r.text()).then((t) => {
				const bin = atob(t.trim());
				const out = new Uint8Array(bin.length);
				for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
				return new Response(out, { status: 200, headers: { 'Content-Type': 'application/octet-stream' } });
			});
		}
		if (!/(^|\\/)index\\.wasm(\\?|$)/.test(url)) return origFetch(input, init);
		return Promise.all(parts.map((p) => origFetch(p).then((r) => {
			if (!r.ok) throw new Error('Failed to load ' + p + ': ' + r.status);
			return r.arrayBuffer();
		}))).then((bufs) => new Response(new Blob(bufs), {
			status: 200, headers: { 'Content-Type': 'application/wasm' },
		}));
	};
})();
</script>
"""


def main(src: str, dst: str) -> None:
    os.makedirs(dst, exist_ok=True)
    for f in os.listdir(src):
        if f in ("index.wasm", "index.pck", "index.html") or f.endswith((".import", ".apple-touch-icon.png")):
            continue
        shutil.copy(os.path.join(src, f), dst)
    wasm = open(os.path.join(src, "index.wasm"), "rb").read()
    half = (len(wasm) + 1) // 2
    open(os.path.join(dst, "index.part1.wasm"), "wb").write(wasm[:half])
    open(os.path.join(dst, "index.part2.wasm"), "wb").write(wasm[half:])
    pck = open(os.path.join(src, "index.pck"), "rb").read()
    open(os.path.join(dst, "index.pck.txt"), "w").write(base64.b64encode(pck).decode())
    html = open(os.path.join(src, "index.html"), encoding="utf-8").read()
    tag = '<script src="index.js"></script>'
    assert tag in html, "unexpected Godot HTML shell"
    html = html.replace(tag, LOADER + "\t\t" + tag, 1)
    open(os.path.join(dst, "index.html"), "w", encoding="utf-8").write(html)
    print("packaged ->", dst)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
