## Why

`\string\[` 印出的是字元，位置更新卻把它當成展示式的開頭（#157）。

## What Changes

- `\string` 後面的 token 不算分隔符。

## Non-Goals

- `\verb` 以外的其他字面寫法。

## Impact

- Affected specs: location-refresh
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
  - Removed: (none)
