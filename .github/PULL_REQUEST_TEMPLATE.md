## Summary

Describe what changed and why.

## Component Affected

- [ ] ApexDrive Mobile (`mobile/`)
- [ ] ApexDrive Windows Hub (`windows_hub/`)
- [ ] Documentation (`docs/` / `README.md`)
- [ ] Repository / CI Config

## Verification Checklist

- [ ] `cd mobile && flutter analyze` passes with 0 issues
- [ ] `cd mobile && flutter test` passes all tests
- [ ] `cd windows_hub && python -m unittest discover -s tests -v` passes all tests
- [ ] WebSocket changes remain compatible with `docs/PROTOCOL.md` (or update both `mobile/` and `windows_hub/` + docs)
- [ ] No compiled binaries (`.exe`, `.apk`, `.msi`), keystores, or local IPs/secrets included
