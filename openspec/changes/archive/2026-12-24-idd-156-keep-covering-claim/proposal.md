## Why

已經正確、含結尾 `\]` 的位置會被 `refresh-prop-locations.py` 改短，結束碼還是 0（#156）。

## What Changes

- 存著的位置涵蓋新算出的範圍，而多出來的行都不印出東西、最外面那一行是命題自己的分隔符時，保留存著的位置。

## Non-Goals

- 其他情形照舊更正。

## Impact

- Affected specs: location-refresh
- Affected code:
  - New: (none)
  - Modified: plugins/propositions/scripts/refresh-prop-locations.py, tests/test_refresh_prop_locations.py, CHANGELOG.md
  - Removed: (none)
