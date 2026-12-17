# Third-party notice

`payload/mods/folder-picker-*` and `payload/layouts/folder-picker.*` come from
[frostbun/herdr-folder-picker](https://github.com/frostbun/herdr-folder-picker),
MIT licence (copy: `LICENSE-upstream-frostbun`).

Local modifications:

- `folder-picker-space/main.js`: `space.new` also passes `argv: ["claude"]`.
- `folder-picker-menu/main.js`: Claude sorted first in the agent list; the
  "Terminal" row moved below the agent list.
- `folder-picker-side`, `folder-picker-tabs`, layout: unmodified
  (generated `gpui-kit.d.ts` / `jsconfig.json` omitted).
- `payload/keys.patch.json`, `scripts/`, docs: original to this repo.
