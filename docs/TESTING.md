# Testing

Run backend tests from `backend/`:

```bash
pytest -q
```

Tests cover Tamil-English workflow detection, returned-ID validity, and payment-control filtering. Manual device checks must verify accessibility permission denial, missing Tamil TTS, backend outage, overlay tap-through, scrolling, unexpected app switches, cancellation, and the target app's current UI exposure. Do not claim third-party app compatibility without a physical-device run.
