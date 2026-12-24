## Why

公式裡文字盒的引數有註解時，或用了清單外的文字盒時，位置更新會少算一行（#159）。

## What Changes

- 文字盒的引數照 TeX 讀：註解裡的大括號不算。
- 命令與引數之間的註解略過。
- 清單加九個文字盒。

## Non-Goals

- 使用者自己定義的文字盒。

## Impact

- Affected specs: location-refresh
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
  - Removed: (none)
