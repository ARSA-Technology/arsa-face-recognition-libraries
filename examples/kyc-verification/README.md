# KYC Identity Verification

Identity verification workflow using the ARSA Face Recognition API: selfie vs ID photo matching with liveness detection.

## Setup

```bash
npm install
export ARSA_API_KEY="your-api-key"
```

## Usage

```bash
node index.js
```

The example performs:
1. **Liveness check** — detects spoofs (photos, screens, masks)
2. **Face verification** — compares selfie with ID photo (1:1)
3. **Age estimation** — estimates age for age-restricted services

## Get API Key

Sign up free at [faceapi.arsa.technology](https://faceapi.arsa.technology/auth/register) — 100 API calls/month included.
